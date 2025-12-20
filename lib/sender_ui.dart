import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:math';
import 'constants.dart';
import 'profilescreen.dart';

// ===== finalfixcode =====
// Real-time status alert for both sender and receiver
Future<void> sendStatusAlert({
  required String senderSpecialUserId,
  required String receiverSpecialUserId,
  required String trackingId,
  required String status,
  required String statusMessage,
}) async {
  try {
    // Get sender and receiver details from Firestore
    final senderDoc = await FirebaseFirestore.instance
        .collection('users')
        .where('special_user_id', isEqualTo: senderSpecialUserId)
        .limit(1)
        .get();

    final receiverDoc = await FirebaseFirestore.instance
        .collection('users')
        .where('special_user_id', isEqualTo: receiverSpecialUserId)
        .limit(1)
        .get();

    String senderName = 'Unknown Sender';
    String receiverName = 'Unknown Receiver';

    if (senderDoc.docs.isNotEmpty) {
      senderName = senderDoc.docs.first['name'] ?? 'Unknown Sender';
    }

    if (receiverDoc.docs.isNotEmpty) {
      receiverName = receiverDoc.docs.first['name'] ?? 'Unknown Receiver';
    }

    // Notification message based on status
    String alertTitle = 'Parcel Status Update';
    String alertMessage = '';

    switch (status.toLowerCase()) {
      case 'picked_up':
        alertMessage = '$senderName picked up your parcel. $statusMessage';
        break;
      case 'in_transit':
        alertMessage = 'Your parcel is on the way. $statusMessage';
        break;
      case 'delivered':
        alertMessage = 'Your parcel has been delivered! $statusMessage';
        break;
      case 'failed':
        alertMessage = 'Delivery attempt failed. $statusMessage';
        break;
      default:
        alertMessage = statusMessage;
    }

    // Send alert to RECEIVER
    await FirebaseFirestore.instance.collection('notifications').add({
      'receiver_special_user_id': receiverSpecialUserId,
      'sender_special_user_id': senderSpecialUserId,
      'sender_name': senderName,
      'receiver_name': receiverName,
      'title': alertTitle,
      'message': alertMessage,
      'tracking_id': trackingId,
      'status': status,
      'alert_type': 'status_update',
      'is_read': false,
      'created_at': FieldValue.serverTimestamp(),
    });

    // Send alert to SENDER
    await FirebaseFirestore.instance.collection('notifications').add({
      'receiver_special_user_id': senderSpecialUserId,
      'sender_special_user_id': senderSpecialUserId,
      'sender_name': senderName,
      'receiver_name': receiverName,
      'title': alertTitle,
      'message': 'Your parcel to $receiverName: $alertMessage',
      'tracking_id': trackingId,
      'status': status,
      'alert_type': 'status_update',
      'is_read': false,
      'created_at': FieldValue.serverTimestamp(),
    });

    debugPrint('✓ Status alert sent to both sender and receiver');
    debugPrint('✓ Tracking ID: $trackingId');
    debugPrint('✓ Status: $status');
  } catch (e) {
    debugPrint('✗ Error sending status alert: $e');
  }
}

// ===== Main Sender Home Screen =====
class SenderHomeScreen extends StatefulWidget {
  final String senderName;

  const SenderHomeScreen({Key? key, required this.senderName})
    : super(key: key);

  @override
  State<SenderHomeScreen> createState() => _SenderHomeScreenState();
}

class _SenderHomeScreenState extends State<SenderHomeScreen> {
  int _selectedIndex = 0;
  String _senderSpecialUserId = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSenderSpecialUserId();
    // Start listening for real-time updates after loading user ID
    Future.delayed(const Duration(milliseconds: 500), () {
      _listenForParcelStatusUpdates();
      //_listenForArduinoAlerts();
    });
  }

  Future<void> _loadSenderSpecialUserId() async {
    try {
      // Get current user from Firebase Auth
      User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null) {
        // Fetch user document from Firestore using UID
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();

        if (userDoc.exists) {
          setState(() {
            _senderSpecialUserId =
                userDoc.data()?['special_user_id'] ?? currentUser.uid;
            _isLoading = false;
          });
          print('✅ Loaded special_user_id: $_senderSpecialUserId');
        } else {
          // Fallback to UID if document doesn't exist
          setState(() {
            _senderSpecialUserId = currentUser.uid;
            _isLoading = false;
          });
          print('⚠️ User document not found, using UID as special_user_id');
        }
      } else {
        // No user logged in, use sender name as fallback
        setState(() {
          _senderSpecialUserId = widget.senderName;
          _isLoading = false;
        });
        print('⚠️ No user logged in, using senderName as special_user_id');
      }
    } catch (e) {
      print('❌ Error loading special_user_id: $e');
      setState(() {
        _senderSpecialUserId = widget.senderName;
        _isLoading = false;
      });
    }
  }

  // Listen for real-time parcel status updates from Realtime Database
  void _listenForParcelStatusUpdates() {
    try {
      // Get reference to the Realtime Database
      final database = FirebaseDatabase.instance.ref();

      // Listen for all parcel status changes
      database.child('parcels').onValue.listen((event) {
        if (event.snapshot.exists) {
          final parcels = event.snapshot.value as Map<dynamic, dynamic>?;
          if (parcels != null) {
            parcels.forEach((key, value) {
              final parcelData = value as Map<dynamic, dynamic>;
              final senderSpecialUserId = parcelData['sender_special_user_id'];
              final receiverSpecialUserId =
                  parcelData['receiver_special_user_id'];
              final trackingId = parcelData['tracking_id'];
              final status = parcelData['status'] ?? 'pending';
              final statusMessage = parcelData['status_message'] ?? '';

              // Only send alert if this is sender's parcel or receiver's parcel
              if (senderSpecialUserId == _senderSpecialUserId ||
                  receiverSpecialUserId == _senderSpecialUserId) {
                sendStatusAlert(
                  senderSpecialUserId: senderSpecialUserId.toString(),
                  receiverSpecialUserId: receiverSpecialUserId.toString(),
                  trackingId: trackingId.toString(),
                  status: status.toString(),
                  statusMessage: statusMessage.toString(),
                );
              }
            });
          }
        }
      });
    } catch (e) {
      debugPrint('✗ Error listening for parcel status updates: $e');
    }
  }

  // Listen for Arduino alerts from Realtime Database (Latest parcel only)
  void _listenForArduinoAlerts() {
    try {
      final database = FirebaseDatabase.instance.ref();

      // Get the latest parcel first
      FirebaseFirestore.instance
          .collection('delivery_requests')
          .orderBy('created_at', descending: true)
          .limit(1)
          .get()
          .then((querySnapshot) {
            if (querySnapshot.docs.isNotEmpty) {
              final latestParcel = querySnapshot.docs.first.data();
              final latestTrackingId = latestParcel['tracking_id'] ?? '';
              final receiverSpecialUserId =
                  latestParcel['receiver_special_user_id'] ?? '';
              final senderSpecialUserId =
                  latestParcel['sender_special_user_id'] ?? '';

              debugPrint('✓ Latest parcel tracking ID: $latestTrackingId');

              // Listen ONLY for alerts matching the latest parcel
              database.child('alerts').onValue.listen((event) {
                if (event.snapshot.exists) {
                  final alerts = event.snapshot.value as Map<dynamic, dynamic>?;
                  if (alerts != null) {
                    alerts.forEach((key, value) {
                      final alertData = value as Map<dynamic, dynamic>;
                      final alertTrackingId = alertData['tracking_id'];

                      // Only process alerts for the latest parcel
                      if (alertTrackingId.toString() == latestTrackingId) {
                        final alertMessage =
                            alertData['message'] ?? 'Alert received';
                        final alertType =
                            alertData['alert_type'] ?? 'sensor_alert';

                        debugPrint(
                          '✓ Alert for latest parcel: $alertTrackingId',
                        );

                        // Send alert to both sender and receiver
                        _createArduinoNotification(
                          trackingId: latestTrackingId,
                          message: alertMessage.toString(),
                          alertType: alertType.toString(),
                          receiverSpecialUserId: receiverSpecialUserId,
                          senderSpecialUserId: senderSpecialUserId,
                        );
                      }
                    });
                  }
                }
              });
            }
          })
          .catchError((error) {
            debugPrint('✗ Error fetching latest parcel: $error');
          });
    } catch (e) {
      debugPrint('✗ Error listening for Arduino alerts: $e');
    }
  }

  // Create notification from Arduino alert
  Future<void> _createArduinoNotification({
    required String trackingId,
    required String message,
    required String alertType,
    required String receiverSpecialUserId,
    required String senderSpecialUserId,
  }) async {
    try {
      // Get sender and receiver names
      final senderDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('special_user_id', isEqualTo: senderSpecialUserId)
          .limit(1)
          .get();

      final receiverDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('special_user_id', isEqualTo: receiverSpecialUserId)
          .limit(1)
          .get();

      String senderName = 'Unknown Sender';
      String receiverName = 'Unknown Receiver';

      if (senderDoc.docs.isNotEmpty) {
        senderName = senderDoc.docs.first['name'] ?? 'Unknown Sender';
      }

      if (receiverDoc.docs.isNotEmpty) {
        receiverName = receiverDoc.docs.first['name'] ?? 'Unknown Receiver';
      }

      String notificationTitle = '';
      String notificationMessage = '';

      // Customize notification based on alert type
      switch (alertType.toLowerCase()) {
        case 'temperature':
          notificationTitle = '🌡️ Temperature Alert';
          notificationMessage =
              'Temperature alert for parcel $trackingId: $message';
          break;
        case 'humidity':
          notificationTitle = '💧 Humidity Alert';
          notificationMessage =
              'Humidity alert for parcel $trackingId: $message';
          break;
        case 'vibration':
          notificationTitle = '📳 Vibration Alert';
          notificationMessage = 'High vibration detected: $message';
          break;
        case 'tilt':
          notificationTitle = '⚠️ Tilt Alert';
          notificationMessage = 'Parcel tilt detected: $message';
          break;
        case 'door_open':
          notificationTitle = '🚪 Door Alert';
          notificationMessage = 'Door opened unexpectedly: $message';
          break;
        default:
          notificationTitle = '⚡ Alert';
          notificationMessage = message;
      }

      // Send notification to RECEIVER
      await FirebaseFirestore.instance.collection('notifications').add({
        'receiver_special_user_id': receiverSpecialUserId,
        'sender_special_user_id': senderSpecialUserId,
        'sender_name': senderName,
        'receiver_name': receiverName,
        'title': notificationTitle,
        'message': notificationMessage,
        'tracking_id': trackingId,
        'alert_type': alertType,
        'is_read': false,
        'created_at': FieldValue.serverTimestamp(),
        'priority': 'high',
      });

      // Send notification to SENDER
      await FirebaseFirestore.instance.collection('notifications').add({
        'receiver_special_user_id': senderSpecialUserId,
        'sender_special_user_id': senderSpecialUserId,
        'sender_name': senderName,
        'receiver_name': receiverName,
        'title': notificationTitle,
        'message':
            'Alert on your parcel to $receiverName: $notificationMessage',
        'tracking_id': trackingId,
        'alert_type': alertType,
        'is_read': false,
        'created_at': FieldValue.serverTimestamp(),
        'priority': 'high',
      });

      debugPrint('✓ Arduino alert notification created');
      debugPrint('✓ Alert Type: $alertType');
      debugPrint('✓ Tracking ID: $trackingId');
    } catch (e) {
      debugPrint('✗ Error creating Arduino notification: $e');
    }
  }

  List<Widget> get _widgetOptions => [
    _SenderDashboardTab(
      senderName: widget.senderName,
      senderSpecialUserId: _senderSpecialUserId,
    ),
    _NotificationTab(mySpecialUserId: _senderSpecialUserId),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.darkSlateBlue,
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.goldenYellow),
        ),
      );
    }

    Widget currentBody = _widgetOptions.elementAt(_selectedIndex);

    return Scaffold(
      backgroundColor: AppColors.darkSlateBlue,
      appBar: AppBar(
        title: Text(
          'Hello, ${widget.senderName}',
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
                    decoration: const BoxDecoration(
                      color: AppColors.darkSlateBlue,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(30.0),
                        topRight: Radius.circular(30.0),
                      ),
                    ),
                    child: currentBody,
                  ),
                ),
              ],
            )
          : currentBody,
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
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

// ===== Dashboard Tab =====
class _SenderDashboardTab extends StatelessWidget {
  final String senderName;
  final String senderSpecialUserId;

  const _SenderDashboardTab({
    required this.senderName,
    required this.senderSpecialUserId,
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
                  title: 'Delivery Request',
                  subtitle: 'Request a new parcel for delivery.',
                  icon: Icons.local_shipping_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => _SendParcelFormScreen(
                          senderSpecialUserId: senderSpecialUserId,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 15),
                _ParcelTypeCard(
                  title: 'My Parcels',
                  subtitle: 'View parcels assigned to you.',
                  icon: Icons.pending_actions,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ViewMyParcelsScreen(
                          mySpecialUserId: senderSpecialUserId,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 15),
                // ✅ Check if user has parcels before showing Track Parcel option
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('delivery_requests')
                      .where(
                        'receiver_special_user_id',
                        isEqualTo: senderSpecialUserId,
                      )
                      .limit(1)
                      .snapshots(),
                  builder: (context, snapshot) {
                    bool hasParcels =
                        snapshot.hasData && snapshot.data!.docs.isNotEmpty;

                    if (hasParcels) {
                      // User has parcels - show active Track Parcel button
                      return _ParcelTypeCard(
                        title: 'Track Parcel',
                        subtitle: 'Track your parcel in real-time.',
                        icon: Icons.map,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const TrackParcelScreen(),
                            ),
                          );
                        },
                      );
                    } else {
                      // No parcels - show disabled button with message
                      return Opacity(
                        opacity: 0.6,
                        child: _ParcelTypeCard(
                          title: 'Track Parcel',
                          subtitle: 'No assigned parcels to track.',
                          icon: Icons.map_outlined,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '📦 You have no assigned parcels to track',
                                        style: TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: Colors.orange,
                                duration: Duration(seconds: 3),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                        ),
                      );
                    }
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
                        subtitle: 'Data intelligent analysis',
                        backgroundColor: AppColors.goldenYellow,
                        onTap: () {},
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _PromoCard(
                        title: 'People Finder',
                        subtitle: 'Find people and view their details easily',
                        backgroundColor: AppColors.darkSlateBlue.withOpacity(
                          0.8,
                        ),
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
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTab extends StatelessWidget {
  final String mySpecialUserId;

  const _NotificationTab({required this.mySpecialUserId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .where('receiver_special_user_id', isEqualTo: mySpecialUserId)
          //.orderBy('created_at', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.goldenYellow),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading notifications: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'No notifications yet',
              style: TextStyle(fontSize: 16, color: AppColors.charcoalBlack),
            ),
          );
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            var data = doc.data() as Map<String, dynamic>;
            bool isRead = data['is_read'] ?? false;
            String alertType = data['alert_type'] ?? 'status_update';

            // Determine icon based on alert type
            IconData notificationIcon = Icons.local_shipping;
            Color iconColor = AppColors.goldenYellow;

            switch (alertType.toLowerCase()) {
              case 'temperature':
                notificationIcon = Icons.thermostat;
                iconColor = Colors.orange;
                break;
              case 'humidity':
                notificationIcon = Icons.water_drop;
                iconColor = Colors.blue;
                break;
              case 'vibration':
                notificationIcon = Icons.vibration;
                iconColor = Colors.red;
                break;
              case 'tilt':
                notificationIcon = Icons.sync_alt;
                iconColor = Colors.orange;
                break;
              case 'door_open':
                notificationIcon = Icons.door_front_door;
                iconColor = Colors.red;
                break;
              case 'status_update':
                notificationIcon = Icons.local_shipping;
                iconColor = AppColors.goldenYellow;
                break;
            }

            return Card(
              elevation: 2,
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: CircleAvatar(
                  backgroundColor: isRead
                      ? iconColor.withOpacity(0.3)
                      : iconColor,
                  child: Icon(
                    notificationIcon,
                    color: isRead ? Colors.grey : Colors.white,
                    size: 20,
                  ),
                ),
                title: Text(
                  data['title'] ?? 'New Parcel',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkSlateBlue,
                    decoration: isRead ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      data['message'] ?? 'You have a new parcel',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.charcoalBlack.withOpacity(0.7),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID: ${data['tracking_id'] ?? 'N/A'}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.goldenYellow,
                          shape: BoxShape.circle,
                        ),
                      ),
                    if (isRead)
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 20,
                      ),
                  ],
                ),
                onTap: () {
                  _showNotificationDetails(context, doc.id, data);
                },
              ),
            );
          },
        );
      },
    );
  }

  void _showNotificationDetails(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                data['title'] ?? 'Parcel Notification',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkSlateBlue,
                ),
              ),
              const SizedBox(height: 15),
              const Divider(),
              _buildDetailRow('From:', data['sender_name'] ?? 'Unknown'),
              _buildDetailRow('To:', data['receiver_name'] ?? 'Unknown'),
              _buildDetailRow('Tracking ID:', data['tracking_id'] ?? 'N/A'),
              _buildDetailRow('PIN:', data['pin'] ?? 'N/A'),
              _buildDetailRow(
                'Description:',
                data['parcel_description'] ?? 'N/A',
              ),
              _buildDetailRow(
                'Status:',
                data['is_read'] ? '✓ Read' : '● Unread',
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        _markAsRead(docId);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.goldenYellow,
                      ),
                      child: const Text(
                        'Mark as Read',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.darkSlateBlue,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.charcoalBlack,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _markAsRead(String docId) {
    FirebaseFirestore.instance
        .collection('notifications')
        .doc(docId)
        .update({'is_read': true})
        .then((_) {
          debugPrint('✓ Notification marked as read');
        })
        .catchError((error) {
          debugPrint('✗ Error marking notification as read: $error');
        });
  }
}

// ===== SEND PARCEL FORM SCREEN =====
class _SendParcelFormScreen extends StatefulWidget {
  final String senderSpecialUserId;

  const _SendParcelFormScreen({required this.senderSpecialUserId});

  @override
  State<_SendParcelFormScreen> createState() => _SendParcelFormScreenState();
}

class _SendParcelFormScreenState extends State<_SendParcelFormScreen> {
  final TextEditingController receiverNameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController weightController = TextEditingController();
  final TextEditingController receiverSpecialUserIdController =
      TextEditingController();

  String qrData = "";
  bool isQrGenerated = false;
  bool isSending = false;
  String _generateCompactQrString() {
    // We MUST limit text length or the QR code will become too complex for the OLED
    String cleanAddress = addressController.text.replaceAll(
      '\n',
      ' ',
    ); // Remove newlines
    String shortAddress = cleanAddress.length > 15
        ? cleanAddress.substring(0, 15) // Limit address to 15 chars
        : cleanAddress;

    String shortSender = widget.senderSpecialUserId.length > 8
        ? widget.senderSpecialUserId.substring(0, 8) // Limit sender to 8 chars
        : widget.senderSpecialUserId;

    String shortReceiver = receiverNameController.text.length > 8
        ? receiverNameController.text.substring(
            0,
            8,
          ) // Limit receiver to 8 chars
        : receiverNameController.text;

    // Format: S:Sender|R:Receiver|P:Phone|A:Address
    // resulting string is approx 50-60 chars, fitting in QR Version 4
    return "S:$shortSender|R:$shortReceiver|P:${phoneController.text}|A:$shortAddress";
  }

  String generatePin() {
    final random = Random();
    return (1000 + random.nextInt(9000)).toString();
  }

  Future<String?> _fetchReceiverEmailFromFirebase(
    String receiverSpecialUserId,
  ) async {
    try {
      // Search for user by special_user_id in Firestore
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('special_user_id', isEqualTo: receiverSpecialUserId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        String email = querySnapshot.docs.first['email'] ?? '';
        debugPrint('✓ Found receiver email: $email');
        return email;
      } else {
        debugPrint(
          '✗ No user found with special_user_id: $receiverSpecialUserId',
        );
        return null;
      }
    } catch (e) {
      debugPrint('✗ Error fetching receiver email: $e');
      return null;
    }
  }

  Future<void> _sendParcelNotificationEmail({
    required String receiverEmail,
    required String receiverName,
    required String senderEmail,
    required String trackingId,
    required String pin,
    required String address,
    required String description,
  }) async {
    try {
      // Create email notification document in Firestore
      // This will be processed by a Cloud Function to send actual emails
      await FirebaseFirestore.instance.collection('email_notifications').add({
        'recipient_email': receiverEmail,
        'recipient_name': receiverName,
        'sender_email': senderEmail,
        'tracking_id': trackingId,
        'pin': pin,
        'address': address,
        'description': description,
        'subject': 'You have a parcel from $senderEmail',
        'message':
            '''
Dear $receiverName,

You have received a parcel delivery notification!

📦 Parcel Details:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Sender Email: $senderEmail
Description: $description
Delivery Address: $address

📌 Tracking Information:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Tracking ID: $trackingId
PIN: $pin

⚠️ Important: Keep your PIN safe and do not share it with anyone.

Best regards,
LockMate Delivery System
''',
        'created_at': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      print('✓ Email notification queued for: $receiverEmail');
    } catch (e) {
      print('✗ Error queuing email notification: $e');
    }
  }

  // Send parcel notification to receiver in Firestore
  Future<void> _sendParcelNotification({
    required String senderSpecialUserId,
    required String receiverSpecialUserId,
    required String receiverName,
    required String trackingId,
    required String parcelDescription,
    required String pin,
  }) async {
    try {
      // Get sender name from Firestore
      final senderDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('special_user_id', isEqualTo: senderSpecialUserId)
          .limit(1)
          .get();

      String senderName = 'Unknown Sender';
      if (senderDoc.docs.isNotEmpty) {
        senderName = senderDoc.docs.first['name'] ?? 'Unknown Sender';
      }

      // Create notification in Firestore
      await FirebaseFirestore.instance.collection('notifications').add({
        'receiver_special_user_id': receiverSpecialUserId,
        'sender_special_user_id': senderSpecialUserId,
        'sender_name': senderName,
        'receiver_name': receiverName,
        'title': 'New Parcel Delivery',
        'message':
            'You have a new parcel from $senderName. Tracking ID: $trackingId, PIN: $pin',
        'tracking_id': trackingId,
        'pin': pin,
        'parcel_description': parcelDescription,
        'is_read': false,
        'created_at': FieldValue.serverTimestamp(),
      });

      debugPrint('✓ Notification sent to receiver: $receiverSpecialUserId');
      debugPrint('✓ Sender Name: $senderName');
      debugPrint('✓ Tracking ID: $trackingId');
      debugPrint('✓ PIN: $pin');
    } catch (e) {
      debugPrint('✗ Error sending parcel notification: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // ✅ FIX 1: වැඩිදියුණු කළ Firestore PIN Update Function
  // ═══════════════════════════════════════════════════════════════
  Future<void> _updateLatestPinInFirestore(
    String pin,
    String trackingId,
  ) async {
    try {
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('🔥 FIRESTORE UPDATE STARTING...');
      debugPrint('📌 PIN: $pin');
      debugPrint('📦 Tracking ID: $trackingId');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // Check if user is authenticated
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        debugPrint('❌ ERROR: User not authenticated!');
        throw Exception('User must be logged in to update PIN');
      }
      debugPrint('✅ User authenticated: ${currentUser.email}');

      // Update Firestore Config/LatestPin
      final docRef = FirebaseFirestore.instance
          .collection('Config')
          .doc('LatestPin');

      debugPrint('🔄 Attempting to write to Firestore...');

      await docRef.set({
        'pin': pin,
        'tracking_id': trackingId,
        'updated_at': FieldValue.serverTimestamp(),
        'updated_by': currentUser.email ?? 'unknown',
        'status': 'active',
      }, SetOptions(merge: true));

      debugPrint('✅ Firestore write completed');

      // VERIFY: Read back to confirm
      await Future.delayed(const Duration(milliseconds: 500));
      final snapshot = await docRef.get();

      if (snapshot.exists) {
        final data = snapshot.data();
        debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        debugPrint('✅ FIRESTORE VERIFICATION SUCCESS');
        debugPrint('Stored PIN: ${data?['pin']}');
        debugPrint('Stored Tracking ID: ${data?['tracking_id']}');
        debugPrint('Stored Status: ${data?['status']}');
        debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      } else {
        debugPrint('⚠️ WARNING: Document not found after write');
        throw Exception('Failed to verify Firestore update');
      }
    } catch (e, stackTrace) {
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('❌ FIRESTORE UPDATE FAILED');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // Re-throw to handle in calling function
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // ✅ FIX 2: වැඩිදියුණු කළ Realtime Database PIN Update Function
  // ═══════════════════════════════════════════════════════════════
  Future<void> _updateLatestPinInRealtimeDB(
    String pin,
    String trackingId,
  ) async {
    try {
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('📱 REALTIME DB UPDATE STARTING...');
      debugPrint('📌 PIN: $pin');
      debugPrint('📦 Tracking ID: $trackingId');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // Check authentication
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        debugPrint('❌ ERROR: User not authenticated!');
        throw Exception('User must be logged in');
      }
      debugPrint('✅ User authenticated: ${currentUser.email}');

      // IMPORTANT: Match the structure shown in Firebase Console
      // Path: Config/LatestPin
      final DatabaseReference ref = FirebaseDatabase.instance
          .ref('Config')
          .child('LatestPin');

      debugPrint('🔄 Attempting to write to Realtime DB Config/LatestPin...');

      await ref.set({
        'pin': pin,
        'tracking_id': trackingId,
        'updated_at': ServerValue.timestamp,
        'updated_by': currentUser.email ?? 'unknown',
        'status': 'active',
      });

      debugPrint('✅ Realtime DB write completed');

      // VERIFY: Read back to confirm
      await Future.delayed(const Duration(milliseconds: 500));
      final snapshot = await ref.get();

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        debugPrint('✅ REALTIME DB VERIFICATION SUCCESS');
        debugPrint('Stored PIN: ${data['pin']}');
        debugPrint('Stored Tracking ID: ${data['tracking_id']}');
        debugPrint('Stored Status: ${data['status']}');
        debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      } else {
        debugPrint('⚠️ WARNING: Data not found after write');
        throw Exception('Failed to verify Realtime DB update');
      }
    } catch (e, stackTrace) {
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('❌ REALTIME DB UPDATE FAILED');
      debugPrint('Error: $e');
      debugPrint('Error type: ${e.runtimeType}');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // Re-throw to handle in calling function
      rethrow;
    }
  }

  Widget _buildInputField({
    required String labelText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    required TextEditingController controller,
  }) {
    return TextField(
      controller: controller,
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
        contentPadding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 10,
        ),
      ),
      style: const TextStyle(fontSize: 16, color: AppColors.charcoalBlack),
    );
  }

  /// Syncs delivery request updates from Firestore to Realtime Database
  Future<void> syncFirestoreToRealtimeDB({
    required String documentId,
    required Map<String, dynamic> data,
  }) async {
    try {
      final DatabaseReference realtimeDbRef = FirebaseDatabase.instance.ref();

      await realtimeDbRef
          .child('delivery_requests')
          .child(documentId)
          .update(data);

      debugPrint('✅ Synced update to Realtime Database');
    } catch (e) {
      debugPrint('❌ Error syncing to Realtime DB: $e');
    }
  }

  /// Build minimal QR code for OLED display (120x120px)
  Widget _buildMinimalQrCode(String qrData) {
    return Center(
      child: Container(
        width: 120,
        height: 120,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.darkSlateBlue, width: 2),
          borderRadius: BorderRadius.circular(4),
          color: Colors.white,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.qr_code_2,
              size: 60,
              color: AppColors.darkSlateBlue,
            ),
            const SizedBox(height: 4),
            Text(
              'QR Code\n120×120',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                color: AppColors.darkSlateBlue.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // ✅ FIX 3: sendToFirestore() with Enhanced PIN Update Logic
  // ═══════════════════════════════════════════════════════════════
  Future<void> sendToFirestore() async {
    if (receiverNameController.text.isEmpty ||
        addressController.text.isEmpty ||
        receiverSpecialUserIdController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Receiver Name, Address, and Special User ID are required!",
          ),
        ),
      );
      return;
    }

    setState(() {
      isSending = true;
    });

    try {
      String pin = generatePin();

      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('🎯 PARCEL CREATION STARTED');
      debugPrint('📌 Generated PIN: $pin');
      debugPrint('⏰ Timestamp: ${DateTime.now()}');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      String qrContentData =
          "${widget.senderSpecialUserId}|${receiverNameController.text}|${addressController.text}";

      User? currentUser = FirebaseAuth.instance.currentUser;
      String senderEmail = currentUser?.email ?? 'Unknown';

      String? receiverEmail = await _fetchReceiverEmailFromFirebase(
        receiverSpecialUserIdController.text,
      );

      if (receiverEmail == null || receiverEmail.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '❌ Could not find receiver email. Please check the Special User ID.',
              ),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
        setState(() {
          isSending = false;
        });
        return;
      }

      DocumentReference docRef = await FirebaseFirestore.instance
          .collection('delivery_requests')
          .add({
            'receiver_name': receiverNameController.text,
            'receiver_email': receiverEmail,
            'phone_number': phoneController.text,
            'address': addressController.text,
            'parcel_description': descriptionController.text,
            'weight': weightController.text,
            'receiver_special_user_id': receiverSpecialUserIdController.text,
            'sender_special_user_id': widget.senderSpecialUserId,
            'sender_email': senderEmail,
            'pin': pin,
            'status': 'pending',
            'created_at': FieldValue.serverTimestamp(),
            'tracking_id': '',
            'qr_code_data': qrContentData,
          });

      String trackingId = 'TRK${docRef.id.substring(0, 8).toUpperCase()}';
      String documentId = docRef.id;

      debugPrint('✅ Tracking ID generated: $trackingId');

      await docRef.update({'tracking_id': trackingId});

      await syncFirestoreToRealtimeDB(
        documentId: documentId,
        data: {
          'receiver_name': receiverNameController.text,
          'receiver_email': receiverEmail,
          'phone_number': phoneController.text,
          'address': addressController.text,
          'parcel_description': descriptionController.text,
          'weight': weightController.text,
          'receiver_special_user_id': receiverSpecialUserIdController.text,
          'sender_special_user_id': widget.senderSpecialUserId,
          'sender_email': senderEmail,
          'pin': pin,
          'status': 'pending',
          'created_at': DateTime.now().millisecondsSinceEpoch,
          'tracking_id': trackingId,
          'qr_code_data': qrContentData,
        },
      );
      await FirebaseDatabase.instance
          .ref("/qrcode/data")
          .set(qrContentData); // OR qrContentData
      // Inside sendToFirestore method
      try {
        debugPrint("Attempting to write to Realtime DB: /qrcode/data");

        await FirebaseDatabase.instance
            .ref("/qrcode/data")
            .set(
              qrContentData,
            ) // Use qrContentData if you want the full details, or trackingId for short
            .then((_) => debugPrint("SUCCESS: Wrote to Realtime DB"))
            .catchError((err) => debugPrint("ERROR writing to RTDB: $err"));
      } catch (e) {
        debugPrint("CRITICAL ERROR writing to RTDB: $e");
      }
      debugPrint('✅ Delivery request synced to Realtime DB');

      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('🔐 STARTING PIN UPDATES');
      debugPrint('📌 PIN to update: $pin');
      debugPrint('📦 Tracking ID: $trackingId');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      bool firestoreSuccess = false;
      bool realtimeDbSuccess = false;
      String firestoreError = '';
      String realtimeDbError = '';

      try {
        debugPrint('🔄 Attempting Firestore update...');
        await _updateLatestPinInFirestore(pin, trackingId);
        firestoreSuccess = true;
        debugPrint('✅ Firestore PIN update: SUCCESS');
      } catch (e) {
        firestoreError = e.toString();
        debugPrint('❌ Firestore PIN update: FAILED - $e');
      }

      await Future.delayed(const Duration(milliseconds: 500));

      try {
        debugPrint('🔄 Attempting Realtime DB update...');
        await _updateLatestPinInRealtimeDB(pin, trackingId);
        realtimeDbSuccess = true;
        debugPrint('✅ Realtime DB PIN update: SUCCESS');
      } catch (e) {
        realtimeDbError = e.toString();
        debugPrint('❌ Realtime DB PIN update: FAILED - $e');
      }

      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('📊 PIN UPDATE SUMMARY:');
      debugPrint(
        'Firestore: ${firestoreSuccess ? "✅ SUCCESS" : "❌ FAILED: $firestoreError"}',
      );
      debugPrint(
        'Realtime DB: ${realtimeDbSuccess ? "✅ SUCCESS" : "❌ FAILED: $realtimeDbError"}',
      );
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // Show detailed error if both failed
      if (!firestoreSuccess && !realtimeDbSuccess) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '❌ PIN update failed!\n'
                'Firestore: $firestoreError\n'
                'Realtime DB: $realtimeDbError',
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 10),
            ),
          );
        }
      }

      // Send email notification to receiver
      await _sendParcelNotificationEmail(
        receiverEmail: receiverEmail,
        receiverName: receiverNameController.text,
        senderEmail: senderEmail,
        trackingId: trackingId,
        pin: pin,
        address: addressController.text,
        description: descriptionController.text,
      );

      await _sendParcelNotification(
        senderSpecialUserId: widget.senderSpecialUserId,
        receiverSpecialUserId: receiverSpecialUserIdController.text,
        receiverName: receiverNameController.text,
        trackingId: trackingId,
        parcelDescription: descriptionController.text,
        pin: pin,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '📬 Notification sent to receiver: ${receiverNameController.text}',
            ),
            duration: const Duration(seconds: 3),
            backgroundColor: Colors.blue,
          ),
        );
      }

      setState(() {
        qrData =
            '''
{
  "sender_id": "${widget.senderSpecialUserId}",
  "receiver_name": "${receiverNameController.text}",
  "phone": "${phoneController.text}",
  "address": "${addressController.text}",
}
''';
        isQrGenerated = true;
        isSending = false;
      });

      String updateStatus = '';
      if (firestoreSuccess && realtimeDbSuccess) {
        updateStatus = '\n✅ PIN updated in both databases';
      } else if (firestoreSuccess) {
        updateStatus = '\n⚠️ PIN updated in Firestore only';
      } else if (realtimeDbSuccess) {
        updateStatus = '\n⚠️ PIN updated in Realtime DB only';
      } else {
        updateStatus = '\n❌ PIN updates failed - check console logs';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "✅ Delivery request created!\n"
              "Tracking ID: $trackingId\n"
              "PIN: $pin"
              "$updateStatus",
            ),
            duration: const Duration(seconds: 8),
            backgroundColor: firestoreSuccess && realtimeDbSuccess
                ? Colors.green
                : Colors.orange,
          ),
        );
      }
    } catch (e, stackTrace) {
      setState(() {
        isSending = false;
      });

      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('❌ CRITICAL ERROR in sendToFirestore');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("❌ Error: $e"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    receiverNameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    descriptionController.dispose();
    weightController.dispose();
    receiverSpecialUserIdController.dispose();
    super.dispose();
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
              controller: receiverNameController,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Receiver\'s Phone Number',
              icon: Icons.phone,
              keyboardType: TextInputType.phone,
              controller: phoneController,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Receiver\'s Address',
              icon: Icons.location_on_outlined,
              maxLines: 3,
              controller: addressController,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Receiver\'s Special User ID',
              icon: Icons.badge_outlined,
              controller: receiverSpecialUserIdController,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Parcel Description',
              icon: Icons.description_outlined,
              maxLines: 2,
              controller: descriptionController,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Weight (kg)',
              icon: Icons.scale,
              keyboardType: TextInputType.number,
              controller: weightController,
            ),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton.icon(
                onPressed: isSending ? null : sendToFirestore,
                icon: isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.local_shipping, color: Colors.white),
                label: Text(
                  isSending ? 'Sending...' : 'Confirm',
                  style: const TextStyle(fontSize: 18, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.goldenYellow,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 5,
                ),
              ),
            ),
            const SizedBox(height: 30),

            if (isQrGenerated) ...[
              const Center(
                child: Text(
                  'Scan for Shipment Details (120x120px - OLED Compatible)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkSlateBlue,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _buildMinimalQrCode(qrData),
              const SizedBox(height: 5),
              const Center(
                child: Text(
                  'Minimal size for IoT OLED Display',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ViewMyParcelsScreen extends StatelessWidget {
  final String mySpecialUserId;

  const ViewMyParcelsScreen({Key? key, required this.mySpecialUserId})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parcels For Me'),
        backgroundColor: AppColors.darkSlateBlue,
      ),
      backgroundColor: AppColors.lightGrey,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('delivery_requests')
            .where('receiver_special_user_id', isEqualTo: mySpecialUserId)
            .orderBy('created_at', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No parcels assigned to you yet',
                style: TextStyle(fontSize: 18, color: AppColors.charcoalBlack),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;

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
                          Text(
                            data['tracking_id'] ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkSlateBlue,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(data['status']),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      _buildInfoRow(
                        'From:',
                        data['sender_special_user_id'] ?? 'Unknown',
                      ),
                      _buildInfoRow(
                        'Description:',
                        data['parcel_description'] ?? 'N/A',
                      ),
                      _buildInfoRow('Weight:', '${data['weight'] ?? 'N/A'} kg'),
                      _buildInfoRow('Address:', data['address'] ?? 'N/A'),
                      _buildInfoRow('PIN:', data['pin'] ?? 'N/A'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                _showParcelDetails(context, data);
                              },
                              icon: const Icon(Icons.info_outline, size: 18),
                              label: const Text('View Details'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.darkSlateBlue,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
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
          const SizedBox(width: 5),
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

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'delivered':
        return Colors.green;
      case 'in_transit':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  void _showParcelDetails(BuildContext context, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(data['tracking_id'] ?? 'Parcel Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Receiver Name:', data['receiver_name']),
              _buildDetailRow(
                'Receiver Email:',
                data['receiver_email'] ?? 'N/A',
              ),
              _buildDetailRow('Phone:', data['phone_number']),
              _buildDetailRow('Address:', data['address']),
              _buildDetailRow('Description:', data['parcel_description']),
              _buildDetailRow('Weight:', '${data['weight']} kg'),
              _buildDetailRow('PIN:', data['pin']),
              _buildDetailRow('Status:', data['status']),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showParcelLocation(BuildContext context, Map<String, dynamic> data) {
    final address = data['address'] ?? 'Delivery Address';
    final trackingId = data['tracking_id'] ?? 'N/A';
    final status = data['status'] ?? 'pending';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Parcel Location',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkSlateBlue,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tracking ID: $trackingId',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkSlateBlue,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: status.toLowerCase() == 'delivered'
                                ? Colors.green
                                : status.toLowerCase() == 'in_transit'
                                ? Colors.orange
                                : Colors.grey,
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
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: Colors.red,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                address,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.charcoalBlack,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Current Status',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.charcoalBlack,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    _buildLocationTimeline(
                      'Pending',
                      'Waiting for pickup',
                      true,
                    ),
                    _buildLocationTimeline(
                      'In Transit',
                      'On the way to destination',
                      status.toLowerCase() == 'in_transit' ||
                          status.toLowerCase() == 'delivered',
                    ),
                    _buildLocationTimeline(
                      'Delivered',
                      'Successfully delivered',
                      status.toLowerCase() == 'delivered',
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

  Widget _buildLocationTimeline(
    String title,
    String description,
    bool completed,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: completed
                      ? Colors.green
                      : Colors.grey.withOpacity(0.3),
                  border: Border.all(
                    color: completed ? Colors.green : Colors.grey,
                    width: 2,
                  ),
                ),
                child: completed
                    ? const Icon(Icons.check, color: Colors.white, size: 20)
                    : null,
              ),
              if (completed)
                Container(width: 2, height: 30, color: Colors.green)
              else
                Container(width: 2, height: 30, color: Colors.grey),
            ],
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkSlateBlue,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87),
          children: [
            TextSpan(
              text: '$label ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value ?? 'N/A'),
          ],
        ),
      ),
    );
  }
}

class TrackParcelScreen extends StatefulWidget {
  const TrackParcelScreen({Key? key}) : super(key: key);

  @override
  State<TrackParcelScreen> createState() => _TrackParcelScreenState();
}

class _TrackParcelScreenState extends State<TrackParcelScreen> {
  late MapController _mapController;

  LatLng _currentLocation = const LatLng(6.0535, 80.2210);
  bool _hasLocationData = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _listenToGpsUpdates();
  }

  void _listenToGpsUpdates() {
    DatabaseReference gpsRef = FirebaseDatabase.instance.ref('gps');

    gpsRef.onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;

      if (data != null) {
        double lat = 0.0;
        double lng = 0.0;

        if (data['lat'] != null) {
          lat = double.tryParse(data['lat'].toString()) ?? 0.0;
        }
        if (data['lng'] != null) {
          lng = double.tryParse(data['lng'].toString()) ?? 0.0;
        }

        if (mounted && lat != 0.0 && lng != 0.0) {
          setState(() {
            _currentLocation = LatLng(lat, lng);
            _hasLocationData = true;
          });

          _mapController.move(_currentLocation, 15.0);
        }
      }
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Tracking'),
        backgroundColor: AppColors.darkSlateBlue,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(6.0535, 80.2210),
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'lk.lockmate.tracking_app',
              ),
              MarkerLayer(
                markers: [
                  if (_hasLocationData)
                    Marker(
                      point: _currentLocation,
                      width: 80,
                      height: 80,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(5),
                              boxShadow: const [
                                BoxShadow(blurRadius: 5, color: Colors.black26),
                              ],
                            ),
                            child: const Text(
                              "My Parcel",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.location_on,
                            color: Colors.red,
                            size: 40,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),

          if (!_hasLocationData)
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 15),
                    Text("Connecting to GPS..."),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

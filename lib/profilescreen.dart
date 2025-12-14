import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'constants.dart';
import 'login.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool isUploading = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<String?> _uploadProfileImage(File imageFile) async {
    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
      debugPrint("🔄 Starting image upload for UID: $uid");

      final ref = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child('$uid.jpg');

      // Set metadata
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedBy': uid,
          'uploadedAt': DateTime.now().toString(),
        },
      );

      debugPrint("📤 Uploading file to: profile_images/$uid.jpg");

      // Upload file
      TaskSnapshot snapshot = await ref.putFile(imageFile, metadata);
      debugPrint("✓ Upload task completed with state: ${snapshot.state}");

      // Get download URL
      String downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint("✓ Download URL obtained: $downloadUrl");

      return downloadUrl;
    } on FirebaseException catch (e) {
      debugPrint("❌ Firebase Storage Error (${e.code}): ${e.message}");
      return null;
    } catch (e) {
      debugPrint("❌ Upload error: $e");
      return null;
    }
  }

  Future<void> _pickImageAndUpload() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked == null) return;

    setState(() => isUploading = true);

    try {
      File imageFile = File(picked.path);

      // Check file size (max 5MB)
      final fileSize = await imageFile.length();
      if (fileSize > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Image size must be less than 5MB"),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() => isUploading = false);
        return;
      }

      String? imageUrl = await _uploadProfileImage(imageFile);

      if (imageUrl != null) {
        String uid = FirebaseAuth.instance.currentUser!.uid;
        debugPrint("Attempting to save image for UID: $uid");
        debugPrint("Image URL: $imageUrl");

        // Save to Firestore using set with merge to create or update
        try {
          final batch = FirebaseFirestore.instance.batch();
          batch.set(
            FirebaseFirestore.instance.collection("users").doc(uid),
            {"profilePic": imageUrl, "profilePicUpdatedAt": DateTime.now()},
            SetOptions(merge: true),
          );
          await batch.commit();

          debugPrint("✓ Image URL saved to Firestore successfully");

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Profile picture updated successfully!"),
                backgroundColor: Colors.green,
              ),
            );
          }
          // Force full rebuild to refresh the image with cache busting
          setState(() => isUploading = false);
        } catch (firestoreError) {
          debugPrint("✗ Firestore Error: $firestoreError");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Failed to save to database: $firestoreError"),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 3),
              ),
            );
          }
          setState(() => isUploading = false);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "❌ Image upload to storage failed - Check Firebase Storage rules",
              ),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 4),
            ),
          );
        }
        debugPrint("❌ Image upload returned null - Storage upload failed");
        setState(() => isUploading = false);
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Storage Error (${e.code}): ${e.message ?? 'Unknown error'}",
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      debugPrint("❌ Firebase Storage Exception: ${e.code} - ${e.message}");
      setState(() => isUploading = false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      debugPrint("Error updating profile pic: $e");
    }

    setState(() => isUploading = false);
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(child: Text("User not logged in."));
    }

    final String uid = currentUser.uid;

    return Scaffold(
      backgroundColor: AppColors.lightGrey,
      appBar: AppBar(
        backgroundColor: AppColors.darkSlateBlue,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection("users").doc(uid).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.darkSlateBlue),
            );
          }

          if (snapshot.hasError || !snapshot.data!.exists) {
            return const Center(child: Text("Failed to load profile data."));
          }

          var data = snapshot.data!.data() as Map<String, dynamic>;
          String? profileImageUrl = data["profilePic"];
          String name = data["name"] ?? "No Name";
          String email = data["email"] ?? "No Email";
          String specialUserId = data["special_user_id"] ?? "Not Set";

          // Add cache busting to force refresh of image
          String? imageUrlWithCache = profileImageUrl != null
              ? "$profileImageUrl?t=${DateTime.now().millisecondsSinceEpoch}"
              : null;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Profile Picture Section
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 70,
                      backgroundColor: AppColors.goldenYellow,
                      backgroundImage: (imageUrlWithCache != null)
                          ? NetworkImage(imageUrlWithCache)
                          : null,
                      child: (imageUrlWithCache == null)
                          ? const Icon(
                              Icons.person,
                              size: 100,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.darkSlateBlue,
                        child: isUploading
                            ? const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : IconButton(
                                icon: const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 22,
                                ),
                                onPressed: _pickImageAndUpload,
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),

                // Name
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkSlateBlue,
                  ),
                ),
                const SizedBox(height: 8),

                const SizedBox(height: 30),

                // Special User ID Card
                _buildInfoCard(
                  icon: Icons.verified_user,
                  title: "Special User ID",
                  subtitle: specialUserId,
                  isEditable: false,
                ),
                const SizedBox(height: 15),

                // Email (Read-only)
                _buildInfoCard(
                  icon: Icons.email,
                  title: "Email",
                  subtitle: email,
                  isEditable: false,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    bool isEditable = false,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(icon, color: AppColors.goldenYellow, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.charcoalBlack,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.charcoalBlack.withOpacity(0.8),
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
    );
  }
}

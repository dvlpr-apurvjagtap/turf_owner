import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  int _currentIndex = 0;

  Future<DocumentSnapshot?> _getOwnerData() async {
    try {
      if (_auth.currentUser?.uid == null) return null;
      return await _firestore
          .collection('owners')
          .doc(_auth.currentUser?.uid)
          .get();
    } catch (e) {
      return null;
    }
  }

  Future<DocumentSnapshot?> _getTurf() async {
    try {
      final snapshot =
          await _firestore
              .collection('turfs')
              .where('ownerId', isEqualTo: _auth.currentUser?.uid)
              .limit(1)
              .get();
      return snapshot.docs.isNotEmpty ? snapshot.docs.first : null;
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Turf Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot?>(
        future: _getOwnerData(),
        builder: (context, ownerSnapshot) {
          if (ownerSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!ownerSnapshot.hasData || ownerSnapshot.data == null) {
            return _buildErrorCard('Owner data not found');
          }

          final ownerData = ownerSnapshot.data!.data() as Map<String, dynamic>;
          final bookingIds = List<String>.from(ownerData['bookings'] ?? []);

          return FutureBuilder<DocumentSnapshot?>(
            future: _getTurf(),
            builder: (context, turfSnapshot) {
              if (turfSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(
                            value: 0,
                            label: Text(
                              'Bookings',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            icon: Icon(Icons.calendar_month),
                          ),
                          ButtonSegment(
                            value: 1,
                            label: Text(
                              'Turf Details',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            icon: Icon(Icons.stadium),
                          ),
                        ],
                        selected: {_currentIndex},
                        onSelectionChanged: (Set<int> newSelection) {
                          setState(() => _currentIndex = newSelection.first);
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _currentIndex,
                      children: [
                        _buildBookingsTab(bookingIds),
                        turfSnapshot.hasData && turfSnapshot.data != null
                            ? _buildTurfDetailsTab(
                              turfSnapshot.data!.data() as Map<String, dynamic>,
                              turfSnapshot.data!.id,
                            )
                            : _buildErrorCard('Turf not found'),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBookingsTab(List<String> bookingIds) {
    if (bookingIds.isEmpty) {
      return _buildEmptyState(
        icon: Icons.calendar_today,
        title: 'No Bookings Yet',
        subtitle: 'Your upcoming bookings will appear here',
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream:
          _firestore
              .collection('bookings')
              .where(FieldPath.documentId, whereIn: bookingIds)
              .orderBy('startTime')
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _buildErrorCard('Error loading bookings');
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.calendar_today,
            title: 'No Bookings Found',
            subtitle: 'Check back later for new bookings',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final booking =
                snapshot.data!.docs[index].data() as Map<String, dynamic>;
            final dateStr = booking['date'] as String;
            final date = DateFormat('yyyy-MM-dd').parse(dateStr);
            final startTime = (booking['startTime'] as Timestamp).toDate();
            final endTime = (booking['endTime'] as Timestamp).toDate();
            final isPending = booking['status'] == 'pending';

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 2,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            booking['turfName'] ?? 'Unknown Turf',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(booking['status']),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            booking['status'].toString().toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_month,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat.yMMMd().format(date),
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.access_time,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${DateFormat.jm().format(startTime)} - ${DateFormat.jm().format(endTime)}',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      Icons.person,
                      'Client:',
                      booking['userName'],
                    ),
                    _buildDetailRow(
                      Icons.phone,
                      'Phone:',
                      booking['userPhone'],
                    ),
                    _buildDetailRow(
                      Icons.payment,
                      'Payment:',
                      booking['paymentMethod'],
                    ),
                    _buildDetailRow(
                      Icons.currency_rupee,
                      'Amount:',
                      '₹${booking['amount']}',
                      isAmount: true,
                    ),
                    if (isPending) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.check, size: 18),
                              label: const Text('APPROVE'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed:
                                  () => _updateBookingStatus(
                                    snapshot.data!.docs[index].id,
                                    'approved',
                                  ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.close, size: 18),
                              label: const Text('REJECT'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed:
                                  () => _updateBookingStatus(
                                    snapshot.data!.docs[index].id,
                                    'rejected',
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value, {
    bool isAmount = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: isAmount ? 16 : null,
                color: isAmount ? Colors.green : Colors.grey[800],
                fontWeight: isAmount ? FontWeight.bold : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTurfDetailsTab(Map<String, dynamic> turf, String turfId) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Image.asset(
                'assets/images/turf.png',
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) =>
                        const Icon(Icons.grass, size: 60, color: Colors.grey),
              ),
              // Image.network(
              //   turf['imageUrl'] ?? 'https://via.placeholder.com/400x200',
              //   height: 200,
              //   width: double.infinity,
              //   fit: BoxFit.cover,
              //   errorBuilder:
              //       (context, error, stackTrace) =>
              //           Icon(Icons.grass, size: 60, color: Colors.grey[400]),
              // ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            turf['name'],
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                turf['location'],
                style: TextStyle(fontSize: 16, color: Colors.grey[700]),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildSectionTitle('Pricing Information'),
          _buildInfoCard(
            children: [
              _buildInfoItem('Hourly Rate', '₹${turf['price']} per hour'),
            ],
          ),
          const SizedBox(height: 20),
          _buildSectionTitle('Available Sports'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                (turf['sports'] as List<dynamic>?)?.map((sport) {
                  return Chip(
                    label: Text(sport.toString()),
                    backgroundColor: Colors.blue[50],
                    labelStyle: const TextStyle(color: Colors.blueGrey),
                  );
                }).toList() ??
                [],
          ),
          const SizedBox(height: 20),
          _buildSectionTitle('Amenities'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                (turf['amenities'] as List<dynamic>?)?.map((amenity) {
                  return Chip(
                    label: Text(amenity.toString()),
                    backgroundColor: Colors.grey[100],
                    labelStyle: TextStyle(color: Colors.grey[800]),
                  );
                }).toList() ??
                [],
          ),
          const SizedBox(height: 20),
          _buildSectionTitle('Description'),
          _buildInfoCard(
            children: [
              Text(
                turf['description'] ?? 'No description provided',
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('EDIT TURF DETAILS'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed:
                  () => Navigator.pushNamed(
                    context,
                    '/edit-turf',
                    arguments: turfId,
                  ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blueGrey,
        ),
      ),
    );
  }

  Widget _buildInfoCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          color: Colors.red[50],
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
        return Colors.green;
      case 'approved':
        return Colors.blue;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _updateBookingStatus(String bookingId, String status) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final bookingDoc =
          await _firestore.collection('bookings').doc(bookingId).get();
      final booking = bookingDoc.data() as Map<String, dynamic>;

      await _firestore.collection('notifications').add({
        'userId': booking['userId'],
        'title': 'Booking ${status.capitalize()}',
        'message':
            'Your booking for ${booking['turfName']} on ${booking['date']} has been $status',
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'bookingId': bookingId,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking $status successfully'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update booking: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}

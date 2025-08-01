import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../home/homescreen.dart';

class TurfRegistration extends StatefulWidget {
  const TurfRegistration({super.key});

  @override
  State<TurfRegistration> createState() => _TurfRegistrationState();
}

class _TurfRegistrationState extends State<TurfRegistration> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = false;

  // Sports selection
  final Map<String, bool> _selectedSports = {
    'Cricket': false,
    'Football': false,
    'Badminton': false,
  };

  // Amenities selection
  final Map<String, bool> _selectedAmenities = {
    'Parking': false,
    'Restrooms': false,
    'Cafeteria': false,
    'Changing Rooms': false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Turf Registration')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: <Widget>[
              // Turf Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Turf Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the turf name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Location
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the location';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Sports Selection
              const Text(
                'Available Sports:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Column(
                children:
                    _selectedSports.keys.map((sport) {
                      return CheckboxListTile(
                        title: Text(sport),
                        value: _selectedSports[sport],
                        onChanged: (bool? value) {
                          setState(() {
                            _selectedSports[sport] = value!;
                          });
                        },
                      );
                    }).toList(),
              ),
              const SizedBox(height: 16),

              // Price
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Price per hour (₹)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the price';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Amenities Selection
              const Text(
                'Amenities:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Column(
                children:
                    _selectedAmenities.keys.map((amenity) {
                      return CheckboxListTile(
                        title: Text(amenity),
                        value: _selectedAmenities[amenity],
                        onChanged: (bool? value) {
                          setState(() {
                            _selectedAmenities[amenity] = value!;
                          });
                        },
                      );
                    }).toList(),
              ),
              const SizedBox(height: 16),

              // Contact Number
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Contact Number',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the contact number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Email
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the email';
                  }
                  if (!value.contains('@')) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Submit Button
              ElevatedButton(
                onPressed: _isLoading ? null : _submitForm,
                child:
                    _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Submit'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      // Check at least one sport is selected
      if (!_selectedSports.containsValue(true)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select at least one sport')),
        );
        return;
      }

      setState(() => _isLoading = true);

      try {
        final user = _auth.currentUser;
        if (user == null) {
          throw Exception('User not logged in');
        }

        // Prepare selected sports
        final selectedSports =
            _selectedSports.entries
                .where((entry) => entry.value)
                .map((entry) => entry.key)
                .toList();

        // Prepare selected amenities
        final selectedAmenities =
            _selectedAmenities.entries
                .where((entry) => entry.value)
                .map((entry) => entry.key)
                .toList();

        // Create turf data
        final turfData = {
          'name': _nameController.text,
          'description': _descriptionController.text,
          'location': _locationController.text,
          'sports': selectedSports,
          'price': double.parse(_priceController.text),
          'amenities': selectedAmenities,
          'phone': _phoneController.text,
          'email': _emailController.text,
          'ownerId': user.uid, // Link to owner
          'createdAt': FieldValue.serverTimestamp(),
          'rating': 0,
          'reviews': 0,
        };

        // Add to Firestore
        await _firestore.collection('turfs').add(turfData);

        // Update owner document with turf reference if needed
        await _firestore.collection('owners').doc(user.uid).update({
          'hasTurf': true,
          'turfCount': FieldValue.increment(1),
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Turf registered successfully!')),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const Homescreen()),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }
}

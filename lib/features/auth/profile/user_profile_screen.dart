import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/models/profile_model.dart';
import '../../../services/api_service.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({
    Key? key,
    required this.profileData,
    this.forceEditMode = false,
    this.mustComplete = false,
  }) : super(key: key);

  final ProfileResponse profileData;
  final bool forceEditMode;
  final bool mustComplete;

  @override
  _UserProfileScreenState createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isDeleting = false;
  late ProfileResponse _profileData;
  DateTime? _selectedDob;

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactNoController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipcodeController = TextEditingController();

  // Dropdown values with proper initialization
  String? _selectedCountry;
  String? _selectedGender;
  String? _selectedListenerType;
  String? _selectedAudioQuality;

  // Dropdown options
  final List<String> _genders = ['Male', 'Female', 'Other'];
  final List<String> _listenerTypes = ['Normal', 'DJ', 'Retail', 'Broadcast'];
  final List<String> _audioQualities = ['Auto', 'Low', 'Medium', 'High'];
  List<String> _countries = [];

  @override
  void initState() {
    super.initState();
    _profileData = widget.profileData;
    _selectedDob = _profileData.data.user.detail.dob != null
        ? DateTime.parse(_profileData.data.user.detail.dob!)
        : null;
    _populateFormFields();
    _isLoading = false;
    _isEditing = widget.forceEditMode || widget.mustComplete;
  }

  bool _isProfileIncomplete() {
    final user = _profileData.data.user;
    final detail = user.detail;

    return user.firstName.isEmpty ||
        user.lastName.isEmpty ||
        detail.contactNo.isEmpty ||
        detail.address.isEmpty ||
        detail.city.isEmpty ||
        detail.state.isEmpty ||
        detail.zipcode.isEmpty ||
        detail.country.isEmpty ||
        detail.gender.isEmpty ||
        user.listenerType.isEmpty ||
        user.audioQuality.isEmpty;
  }

  void _populateFormFields() {
    final user = _profileData.data.user;
    final detail = user.detail;

    _firstNameController.text = user.firstName;
    _lastNameController.text = user.lastName;
    _usernameController.text = user.username;
    _emailController.text = user.email;
    _contactNoController.text = detail.contactNo;
    _addressController.text = detail.address;
    _cityController.text = detail.city;
    _stateController.text = detail.state;
    _zipcodeController.text = detail.zipcode;

    // Handle dropdown values with null checks
    _selectedCountry = detail.country.isNotEmpty ? detail.country : null;
    _selectedGender = detail.gender.isNotEmpty ? detail.gender : null;
    _selectedListenerType = user.listenerType.isNotEmpty ? user.listenerType : null;
    _selectedAudioQuality = user.audioQuality.isNotEmpty ? user.audioQuality : null;

    // Populate countries list
    if (_profileData.data.countries != null) {
      _countries = _profileData.data.countries!.map((c) => c.name).toList();
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final data = {
        'first_name': _firstNameController.text,
        'last_name': _lastNameController.text,
        'username': _usernameController.text,
        'contact_no': _contactNoController.text,
        'address': _addressController.text,
        'city': _cityController.text,
        'state': _stateController.text,
        'zipcode': _zipcodeController.text,
        'country': _selectedCountry,
        'gender': _selectedGender,
        'listener_type': _selectedListenerType,
        'audio_quality': _selectedAudioQuality,
        'dob': _selectedDob?.toIso8601String().split('T')[0],
      };

      data.removeWhere((key, value) => value == null || value.toString().isEmpty);

      final updatedProfile = await _apiService.updateProfile(data: data);

      setState(() {
        _profileData = updatedProfile;
        _isEditing = false;
        _populateFormFields();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Handle navigation if profile was incomplete
      if (widget.mustComplete && !_isProfileIncomplete()) {
        Navigator.pushReplacementNamed(context, '/dashboard');
      }

    } catch (e) {
      String errorMessage = 'Failed to update profile';
      if (e is Exception) {
        errorMessage += ': ${e.toString().replaceAll('Exception: ', '')}';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateProfileImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() => _isLoading = true);
      try {
        final file = File(pickedFile.path);

        // Create data object with all current user data
        final data = {
          'first_name': _firstNameController.text,
          'last_name': _lastNameController.text,
          'username': _usernameController.text,
          'contact_no': _contactNoController.text,
          'address': _addressController.text,
          'city': _cityController.text,
          'state': _stateController.text,
          'zipcode': _zipcodeController.text,
          'country': _selectedCountry,
          'gender': _selectedGender,
          'listener_type': _selectedListenerType,
          'audio_quality': _selectedAudioQuality,
          'dob': _selectedDob?.toIso8601String().split('T')[0],
        };

        // Remove null or empty values
        data.removeWhere((key, value) => value == null || value.toString().isEmpty);

        // Send both the image and user data
        final updatedProfile = await _apiService.updateProfile(
          data: data,
          profileImage: file,
        );

        setState(() {
          _profileData = updatedProfile;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile image updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  // Method to show delete confirmation dialog
  Future<void> _showDeleteConfirmationDialog() async {
    final reasonController = TextEditingController();
    final GlobalKey<FormState> _dialogFormKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: Colors.grey[900],
            title: Text(
              'Delete Account',
              style: TextStyle(
                color: Colors.red,
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Form(
              key: _dialogFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Are you sure you want to delete your account? This action cannot be undone.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16.sp,
                    ),
                  ),
                  SizedBox(height: 20.h),
                  TextFormField(
                    controller: reasonController,
                    maxLines: 3,
                    style: TextStyle(color: Colors.white, fontSize: 16.sp),
                    decoration: InputDecoration(
                      labelText: 'Reason for deletion *',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 16.sp),
                      border: OutlineInputBorder(
                        borderSide: const BorderSide(color: Colors.white70),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Colors.red),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      contentPadding: EdgeInsets.all(12.w),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please provide a reason for account deletion';
                      }
                      if (value.length > 500) {
                        return 'Reason must be less than 500 characters';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 20.h),
                  if (_isDeleting)
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: _isDeleting
                    ? null
                    : () {
                  Navigator.pop(context);
                },
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16.sp,
                  ),
                ),
              ),
              TextButton(
                onPressed: _isDeleting
                    ? null
                    : () async {
                  if (_dialogFormKey.currentState!.validate()) {
                    await _deleteAccount(reasonController.text.trim());
                    Navigator.pop(context);
                  }
                },
                child: Text(
                  'Delete Account',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Method to delete user account
  Future<void> _deleteAccount(String reason) async {
    setState(() => _isDeleting = true);

    try {
      await _apiService.deleteAccount(reason: reason);
      // Account deletion successful
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account Deletion Request successfully'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to login screen after deletion
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
            (route) => false,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete account: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isDeleting = false);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDob ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDob) {
      setState(() => _selectedDob = picked);
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _contactNoController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipcodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (widget.mustComplete && _isProfileIncomplete()) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please complete your profile to continue'),
              backgroundColor: Colors.red,
            ),
          );
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(
            'Profile',
            style: TextStyle(fontSize: 20.sp),
          ),
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          automaticallyImplyLeading: !widget.mustComplete,
          actions: [
            if (!_isEditing && !widget.mustComplete)
              IconButton(
                icon: Icon(Icons.edit, size: 24.w),
                onPressed: () => setState(() => _isEditing = true),
              ),
            if (_isEditing)
              TextButton(
                onPressed: _updateProfile,
                child: Text(
                  'Save',
                  style: TextStyle(color: Colors.white, fontSize: 16.sp),
                ),
              ),
          ],
        ),
        body: _isLoading
            ? Container(
          color: Colors.black,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor:
                  AlwaysStoppedAnimation<Color>(Colors.grey[700]!),
                ),
                SizedBox(height: 20.h),
                Text(
                  'Loading...',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 16.sp,
                  ),
                ),
              ],
            ),
          ),
        )
            : SingleChildScrollView(
          padding: EdgeInsets.all(16.w),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                if (widget.mustComplete)
                  Padding(
                    padding: EdgeInsets.only(bottom: 20.h),
                    child: Text(
                      'Please complete your profile to continue',
                      style: GoogleFonts.roboto(
                        color: Colors.red,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 60.w,
                      backgroundImage:
                      NetworkImage(_profileData.data.user.image),
                    ),
                    if (_isEditing)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: IconButton(
                          icon: Icon(Icons.camera_alt,
                              color: Colors.white, size: 24.w),
                          onPressed: _updateProfileImage,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 20.h),
                _buildSectionHeader('Basic Information'),
                _buildEditableField(
                  label: 'First Name',
                  controller: _firstNameController,
                  enabled: _isEditing,
                ),
                _buildEditableField(
                  label: 'Last Name',
                  controller: _lastNameController,
                  enabled: _isEditing,
                ),
                _buildEditableField(
                  label: 'Username',
                  controller: _usernameController,
                  enabled: _isEditing,
                ),
                _buildEditableField(
                  label: 'Email',
                  controller: _emailController,
                  enabled: false,
                ),
                if (_isEditing) ...[
                  _buildDatePickerField(),
                  _buildEditableField(
                    label: 'Listener Type',
                    controller: TextEditingController(
                        text: _selectedListenerType ?? 'Not set'),
                    enabled: false,
                    isRequired: false,
                  ),
                  _buildDropdown<String>(
                    value: _selectedAudioQuality,
                    items: _audioQualities,
                    label: 'Audio Quality',
                    onChanged: (value) =>
                        setState(() => _selectedAudioQuality = value),
                  ),
                ],
                _buildSectionHeader('Contact Information'),
                _buildEditableField(
                  label: 'Contact Number',
                  controller: _contactNoController,
                  enabled: _isEditing,
                  keyboardType: TextInputType.phone,
                ),
                _buildEditableField(
                  label: 'Address',
                  controller: _addressController,
                  enabled: _isEditing,
                ),
                _buildEditableField(
                  label: 'City',
                  controller: _cityController,
                  enabled: _isEditing,
                ),
                _buildEditableField(
                  label: 'State',
                  controller: _stateController,
                  enabled: _isEditing,
                ),
                _buildEditableField(
                  label: 'Zipcode',
                  controller: _zipcodeController,
                  enabled: _isEditing,
                  keyboardType: TextInputType.text,
                ),
                if (_isEditing) ...[
                  _buildDropdown<String>(
                    value: _selectedCountry,
                    items: _countries,
                    label: 'Country',
                    onChanged: (value) =>
                        setState(() => _selectedCountry = value),
                  ),
                  _buildDropdown<String>(
                    value: _selectedGender,
                    items: _genders,
                    label: 'Gender',
                    onChanged: (value) =>
                        setState(() => _selectedGender = value),
                  ),
                ],
                _buildSectionHeader('Reward Points'),
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    '${_profileData.data.user.rewardPoints} points',
                    style: TextStyle(
                        fontSize: 18.sp, color: Colors.white),
                  ),
                ),
                SizedBox(height: 30.h),

                // Delete Account Section
                _buildSectionHeader('Account Management'),
                Container(
                  width: double.infinity,
                  margin: EdgeInsets.symmetric(vertical: 20.h),
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(15.r),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(20.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Danger Zone',
                          style: GoogleFonts.roboto(
                            color: Colors.red,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Text(
                          'Once you delete your account, there is no going back. '
                              'Please be certain.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14.sp,
                          ),
                        ),
                        SizedBox(height: 20.h),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isDeleting
                                ? null
                                : () => _showDeleteConfirmationDialog(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.withOpacity(0.2),
                              foregroundColor: Colors.red,
                              padding: EdgeInsets.symmetric(
                                  vertical: 15.h, horizontal: 20.w),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                                side: BorderSide(color: Colors.red),
                              ),
                            ),
                            child: _isDeleting
                                ? Row(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20.w,
                                  height: 20.h,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                    AlwaysStoppedAnimation<Color>(
                                        Colors.red),
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Text(
                                  'Deleting...',
                                  style: TextStyle(fontSize: 16.sp),
                                ),
                              ],
                            )
                                : Row(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                Icon(Icons.delete_outline,
                                    size: 20.w),
                                SizedBox(width: 10.w),
                                Text(
                                  'Delete Account',
                                  style: TextStyle(fontSize: 16.sp),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 30.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDatePickerField() {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: InkWell(
        onTap: () => _selectDate(context),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Date of Birth',
            labelStyle: TextStyle(color: Colors.white70, fontSize: 16.sp),
            enabledBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Colors.white70),
              borderRadius: BorderRadius.circular(10.r),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Colors.red),
              borderRadius: BorderRadius.circular(10.r),
            ),
            contentPadding: EdgeInsets.all(16.w),
          ),
          child: Text(
            _selectedDob != null
                ? '${_selectedDob!.day}/${_selectedDob!.month}/${_selectedDob!.year}'
                : 'Select Date',
            style: TextStyle(color: Colors.white, fontSize: 16.sp),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 16.h),
      child: Text(
        title,
        style: GoogleFonts.roboto(
          fontSize: 20.sp,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEditableField({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    bool isRequired = true,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        style: TextStyle(color: Colors.white, fontSize: 16.sp),
        decoration: InputDecoration(
          labelText: isRequired ? '$label *' : label,
          labelStyle: TextStyle(color: Colors.white70, fontSize: 16.sp),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.white70),
            borderRadius: BorderRadius.circular(10.r),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.red),
            borderRadius: BorderRadius.circular(10.r),
          ),
          disabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.grey),
            borderRadius: BorderRadius.circular(10.r),
          ),
          contentPadding: EdgeInsets.all(16.w),
        ),
        validator: isRequired
            ? (value) {
          if (value == null || value.isEmpty) {
            return 'This field is required';
          }
          if (label.toLowerCase().contains('zipcode')) {
            if (value.length < 3) {
              return 'Zipcode is too short';
            }
          }
          return null;
        }
            : null,
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T? value,
    required List<T> items,
    required String label,
    required void Function(T?) onChanged,
    List<String>? displayItems,
    bool isRequired = true,
  }) {
    final effectiveItems = List<T>.from(items);

    if (null is T && !effectiveItems.contains(null)) {
      effectiveItems.insert(0, null as T);
    }

    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: DropdownButtonFormField<T>(
        value: value,
        dropdownColor: Colors.grey[900],
        style: TextStyle(color: Colors.white, fontSize: 16.sp),
        decoration: InputDecoration(
          labelText: isRequired ? '$label *' : label,
          labelStyle: TextStyle(color: Colors.white70, fontSize: 16.sp),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.white70),
            borderRadius: BorderRadius.circular(10.r),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.red),
            borderRadius: BorderRadius.circular(10.r),
          ),
          contentPadding: EdgeInsets.all(16.w),
        ),
        items: effectiveItems.map<DropdownMenuItem<T>>((T? item) {
          final index = item != null ? effectiveItems.indexOf(item) : -1;
          final displayText = item == null
              ? 'Select $label'
              : displayItems != null && index >= 0 && index < displayItems.length
              ? displayItems[index]
              : item.toString();

          return DropdownMenuItem<T>(
            value: item,
            child: Text(
              displayText,
              style: TextStyle(fontSize: 16.sp),
            ),
          );
        }).toList(),
        onChanged: onChanged,
        validator: isRequired
            ? (value) {
          if (value == null) {
            return 'Please select $label';
          }
          return null;
        }
            : null,
      ),
    );
  }
}
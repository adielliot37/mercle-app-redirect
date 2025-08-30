import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:mercle/constants/colors.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../../providers/user_provider.dart';
import '../../../services/auth_service.dart';

class UnderVerificationScreen extends StatefulWidget {
  const UnderVerificationScreen({super.key});

  @override
  State<UnderVerificationScreen> createState() =>
      _UnderVerificationScreenState();
}

class _UnderVerificationScreenState extends State<UnderVerificationScreen> {
  Timer? _verificationTimer;
  bool _isPolling = false;
  int _pollCount = 0;
  static const int _maxPollAttempts = 120; // 10 minutes with 5-second intervals

  @override
  void initState() {
    super.initState();
    // Start polling for verification status after a short delay
    Future.delayed(const Duration(seconds: 3), () {
      _startVerificationPolling();
    });
  }

  @override
  void dispose() {
    _verificationTimer?.cancel();
    super.dispose();
  }

  void _startVerificationPolling() {
    if (_isPolling) return;
    
    setState(() {
      _isPolling = true;
      _pollCount = 0;
    });

    print('🔄 Starting verification status polling...');

    _verificationTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      _pollCount++;
      
      if (_pollCount >= _maxPollAttempts) {
        timer.cancel();
        setState(() {
          _isPolling = false;
        });
        print('⏰ Verification polling timeout after ${_maxPollAttempts * 5 ~/ 60} minutes');
        return;
      }

      await _checkVerificationStatus();
    });
  }

  Future<void> _checkVerificationStatus() async {
    try {
      print('🔍 Checking verification status (attempt $_pollCount/$_maxPollAttempts)...');
      
      // Get current user data to check status
      final result = await AuthService.getCurrentUser();
      
      if (result['success'] == true) {
        final userData = result['user'];
        final status = userData['status']?.toString();
        
        print('📊 Current user status: $status');
        
        if (status == 'verified') {
          print('✅ User verification completed! Navigating...');
          _verificationTimer?.cancel();
          setState(() {
            _isPolling = false;
          });
          
          // Update user provider with new status
          if (mounted) {
            final userProvider = Provider.of<UserProvider>(context, listen: false);
            await userProvider.loadCurrentUser();
            await AuthService.completeOnboarding();
            
            // Navigate to identity/success screen
            Navigator.of(context).pushReplacementNamed('/identity-active');
          }
          return;
        } else if (status == 'failed' || status == 'rejected') {
          print('❌ User verification failed: $status');
          _verificationTimer?.cancel();
          setState(() {
            _isPolling = false;
          });
          
          if (mounted) {
            // Navigate back to face scan with error
            Navigator.of(context).pushReplacementNamed('/face-scan', arguments: {
              'error': 'Verification failed. Please try again.',
            });
          }
          return;
        }
        
        // Status is still 'pending', continue polling
        print('⏳ Verification still pending, continuing to poll...');
      } else {
        print('❌ Error getting user data: ${result['message']}');
      }
    } catch (e) {
      print('❌ Exception during verification check: $e');
    }
  }

  void _checkNow() async {
    print('🔍 Manual verification check triggered');
    await _checkVerificationStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(top: 70.h),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Center(child: SvgPicture.asset("assets/images/logo.svg")),

              Container(
                height: 462.h,
                width: 402.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24.r),
                    topRight: Radius.circular(24.r),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.only(top: 48.h, left: 32.w, right: 32.w),
                  child: Column(
                    children: [
                      Text(
                        'Under verification',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 44.sp,
                          fontFamily: 'HandjetRegular',
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      SizedBox(height: 20.h),
                      Text(
                        'We’ve put your scan under\nthe verification queue, this might take\nsome time, please check back later.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF6C6C6C),
                          fontSize: 16.sp,
                          fontFamily: 'GeistRegular',
                          fontWeight: FontWeight.w400,
                          height: 1.45,
                          letterSpacing: -0.16,
                        ),
                      ),
                      SizedBox(height: 67.h),
                      Container(
                        height: 62.h,
                        width: 338.w,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24.r),
                          color: Color(0xffF5F5F5),
                        ),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Check back after ',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 22.27.sp,
                                  fontFamily: 'HandjetRegular',
                                  fontWeight: FontWeight.w400,
                                  height: 1.45,
                                  letterSpacing: -0.22,
                                ),
                              ),
                              TextSpan(
                                text: '1 hour',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 22.27.sp,
                                  fontFamily: 'HandjetRegular',
                                  fontWeight: FontWeight.w700,
                                  height: 1.45,
                                  letterSpacing: -0.22,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 52.h),
                      // Check Now button
                      GestureDetector(
                        onTap: _checkNow,
                        child: Container(
                          height: 52.h,
                          width: 161.w,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            'Check Now',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.sp,
                              fontFamily: 'GeistRegular',
                              fontWeight: FontWeight.w400,
                              height: 1.12,
                            ),
                          ),
                        ),
                      ),
                      
                      // Polling status indicator
                      if (_isPolling) ...[
                        SizedBox(height: 16.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 12.w,
                              height: 12.h,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              'Checking... ($_pollCount/${_maxPollAttempts})',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12.sp,
                                fontFamily: 'GeistRegular',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

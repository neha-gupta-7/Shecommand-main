import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/emergency_service.dart';

class SOSButton extends StatefulWidget {
  const SOSButton({super.key});

  @override
  State<SOSButton> createState() => _SOSButtonState();
}

class _SOSButtonState extends State<SOSButton> {
  bool _isPressed = false;
  bool _isActivated = false;
  int _countdown = 3;

  void _startCountdown() {
    setState(() {
      _isPressed = true;
      _countdown = 3;
    });

    Future.doWhile(() async {
      if (!_isPressed || _countdown == 0) {
        if (_isPressed && _countdown == 0) {
          _activateSOS();
        }
        setState(() {
          _isPressed = false;
        });
        return false;
      }

      await Future.delayed(const Duration(seconds: 1));
      setState(() {
        _countdown--;
      });
      return true;
    });
  }

  Future<void> _activateSOS() async {
    if (_isActivated) return;

    setState(() => _isActivated = true);

    try {
      final position = await Geolocator.getCurrentPosition();
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser;

      if (user == null) {
        throw Exception('User not logged in');
      }

      final emergency = EmergencyService();
      await emergency.notifyAllEmergencyContacts(user.uid, position);
      await emergency.callPolice();
      await emergency.logEmergencyEvent(
        userId: user.uid,
        location: position,
        type: 'sos_button',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency services and contacts notified'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isActivated = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _startCountdown(),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _isPressed ? Colors.red : Colors.red[300],
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Center(
          child: _isPressed
              ? Text(
                  '$_countdown',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                )
              : const Text(
                  'SOS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }
}
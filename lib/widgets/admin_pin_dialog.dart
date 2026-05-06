import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class AdminPinDialog extends StatefulWidget {
  final String title;
  final String message;

  const AdminPinDialog({
    super.key,
    this.title = 'Verifikasi PIN POS',
    this.message = 'Masukkan PIN untuk menutup sesi kasir.',
  });

  static Future<String?> show(BuildContext context, {String? title, String? message}) {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AdminPinDialog(
        title: title ?? 'Verifikasi PIN POS',
        message: message ?? 'Masukkan PIN untuk menutup sesi kasir.',
      ),
    );
  }

  @override
  State<AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends State<AdminPinDialog> {
  String _pin = '';
  bool _isLoading = false;
  String? _error;

  final Color _primaryColor = const Color(0xFF1B1B2F);

  void _onKeyPress(String value) {
    if (_pin.length < 6) {
      setState(() {
        _pin += value;
        _error = null;
      });
      if (_pin.length == 4) {
        _validate();
      }
    }
  }

  void _onBackspace() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
        _error = null;
      });
    }
  }

  Future<void> _validate() async {
    if (_pin.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final isValid = await auth.validateAdminPin(_pin);

      if (mounted) {
        setState(() => _isLoading = false);
        if (isValid) {
          Navigator.pop(context, _pin);
        } else {
          setState(() {
            _error = 'PIN Salah';
            _pin = ''; // Clear PIN on error
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Terjadi kesalahan';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 320,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              spreadRadius: 5,
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.lock_person_rounded, color: _primaryColor, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              widget.title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: Color(0xFF1B1B2F),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            
            // PIN Display
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                bool isFilled = index < _pin.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isLoading 
                        ? Colors.grey.shade300 
                        : (isFilled ? _primaryColor : Colors.grey.shade200),
                    border: Border.all(
                      color: isFilled ? _primaryColor : Colors.grey.shade300,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),
            
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
            
            const SizedBox(height: 32),
            
            // Numeric Keypad
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: [
                ...['1', '2', '3', '4', '5', '6', '7', '8', '9'].map((val) => _buildKey(val)),
                const SizedBox.shrink(),
                _buildKey('0'),
                _buildKeyIcon(Icons.backspace_rounded, _onBackspace),
              ],
            ),
            
            const SizedBox(height: 24),
            
            if (_isLoading)
              const CircularProgressIndicator()
            else
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'BATAL',
                  style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildKey(String value) {
    return Material(
      color: Colors.grey.shade50,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _isLoading ? null : () => _onKeyPress(value),
        borderRadius: BorderRadius.circular(16),
        child: Center(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1B1B2F),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeyIcon(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Center(
          child: Icon(icon, color: Colors.grey.shade600, size: 24),
        ),
      ),
    );
  }
}

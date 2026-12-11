import 'package:flutter/material.dart';
import '../config/app_theme.dart';

class PasswordStrengthResult {
  final String level;
  final String label;
  final int score;
  final bool meetsStandards;
  final bool minLength;
  final bool hasUpper;
  final bool hasLower;
  final bool hasNumber;
  final bool hasSpecial;

  const PasswordStrengthResult({
    required this.level,
    required this.label,
    required this.score,
    required this.meetsStandards,
    required this.minLength,
    required this.hasUpper,
    required this.hasLower,
    required this.hasNumber,
    required this.hasSpecial,
  });
}

PasswordStrengthResult evaluatePasswordStrength(String rawPassword) {
  final minLength = rawPassword.length >= 8;
  final hasUpper = RegExp(r'[A-Z]').hasMatch(rawPassword);
  final hasLower = RegExp(r'[a-z]').hasMatch(rawPassword);
  final hasNumber = RegExp(r'[0-9]').hasMatch(rawPassword);
  final hasSpecial = RegExp(r'[^A-Za-z0-9\s]').hasMatch(rawPassword);

  final checks = [minLength, hasUpper, hasLower, hasNumber, hasSpecial];
  final score = checks.where((ok) => ok).length;
  final meetsStandards = score == 5;

  final String level;
  final String label;
  if (meetsStandards) {
    level = 'ALTA';
    label = 'Alta';
  } else if (score >= 3) {
    level = 'MEDIA';
    label = 'Media';
  } else {
    level = 'BAJA';
    label = 'Baja';
  }

  return PasswordStrengthResult(
    level: level,
    label: label,
    score: score,
    meetsStandards: meetsStandards,
    minLength: minLength,
    hasUpper: hasUpper,
    hasLower: hasLower,
    hasNumber: hasNumber,
    hasSpecial: hasSpecial,
  );
}

class PasswordStrengthIndicator extends StatelessWidget {
  final String password;

  const PasswordStrengthIndicator({
    super.key,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    final result = evaluatePasswordStrength(password);
    final color = switch (result.level) {
      'ALTA' => AppTheme.emeraldOk,
      'MEDIA' => AppTheme.amberWarn,
      _ => AppTheme.crimsonErr,
    };
    final progress = password.isEmpty
        ? 0.0
        : switch (result.level) {
            'ALTA' => 1.0,
            'MEDIA' => 0.66,
            _ => 0.33,
          };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Seguridad de contraseña',
                style: TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: color.withValues(alpha: 0.5)),
                ),
                child: Text(
                  result.label,
                  style: TextStyle(
                    color: color,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppTheme.bgCharcoal,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 5,
            children: [
              _CheckItem('Mínimo 8 caracteres', result.minLength),
              _CheckItem('1 mayúscula (A-Z)', result.hasUpper),
              _CheckItem('1 minúscula (a-z)', result.hasLower),
              _CheckItem('1 número (0-9)', result.hasNumber),
              _CheckItem('1 símbolo especial', result.hasSpecial),
            ],
          ),
        ],
      ),
    );
  }
}

class _CheckItem extends StatelessWidget {
  final String text;
  final bool ok;

  const _CheckItem(this.text, this.ok);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 14,
          color: ok ? AppTheme.emeraldOk : AppTheme.mutedText,
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 11.5,
            color: ok ? AppTheme.emeraldOk : AppTheme.mutedText,
            fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

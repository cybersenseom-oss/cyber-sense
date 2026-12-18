import 'package:flutter/material.dart';

import '../extensions/context_x.dart';
import '../utils/password_policy.dart';

class PasswordRules extends StatelessWidget {
  const PasswordRules({super.key, required this.password, this.visible = true, this.passColor, this.failColor});

  final String password;
  final bool visible;
  final Color? passColor;
  final Color? failColor;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final rules = [
      (PasswordPolicy.lengthOk(password), s.passwordRuleLength),
      (PasswordPolicy.upperOk(password), s.passwordRuleUpper),
      (PasswordPolicy.lowerOk(password), s.passwordRuleLower),
      (PasswordPolicy.digitOk(password), s.passwordRuleNumber),
      (PasswordPolicy.specialOk(password), s.passwordRuleSpecial),
    ];
    final pass = passColor ?? const Color(0xFF166534);
    final fail = failColor ?? const Color(0xFF991B1B);
    final passIcon = passColor ?? const Color(0xFF1FA971);
    final failIcon = failColor ?? const Color(0xFFD14343);
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        opacity: visible ? 1 : 0,
        child: visible
            ? Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  children: [
                    for (final rule in rules)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Icon(rule.$1 ? Icons.check_circle : Icons.cancel, size: 16, color: rule.$1 ? passIcon : failIcon),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                rule.$2,
                                style: TextStyle(color: rule.$1 ? pass : fail, fontSize: 13, fontWeight: FontWeight.w600, height: 1.25),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              )
            : const SizedBox(width: double.infinity),
      ),
    );
  }
}

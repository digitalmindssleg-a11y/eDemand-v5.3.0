import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

/// "By registering you agree to Terms and Privacy Policy" footer shared by
/// the login, register and OTP screens.
class AuthTermsFooter extends StatelessWidget {
  const AuthTermsFooter({super.key});

  void _openCustomPage(
    final BuildContext context, {
    required final String titleKey,
    required final String pageKey,
  }) {
    Navigator.of(context).pushNamed(
      customPageDetailsRoute,
      arguments: {
        "title": titleKey.translate(context: context),
        "pageKey": pageKey,
      },
    );
  }

  @override
  Widget build(final BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomText(
            "byRegisteringYouAgreeTo".translate(context: context),
            textAlign: TextAlign.center,
            fontWeight: FontWeight.w400,
            color: context.colors.textSecondary,
            fontSize: 12,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomInkWellContainer(
                onTap: () => _openCustomPage(
                  context,
                  titleKey: "termsofservice",
                  pageKey: "customer_terms_conditions",
                ),
                child: CustomText(
                  "termsAndConditions".translate(context: context),
                  color: context.colors.textPrimary,
                  showUnderline: true,
                  fontWeight: FontWeight.w400,
                  fontSize: 12,
                ),
              ),
              CustomText(
                " ${"and".translate(context: context)} ",
                color: context.colors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
              CustomInkWellContainer(
                onTap: () => _openCustomPage(
                  context,
                  titleKey: "privacyAndPolicy",
                  pageKey: "customer_privacy_policy",
                ),
                child: CustomText(
                  "privacyAndPolicy".translate(context: context),
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.w400,
                  showUnderline: true,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

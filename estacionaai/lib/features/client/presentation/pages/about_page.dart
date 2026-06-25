import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';

class AboutPage extends StatelessWidget {
  final bool showAppBar;

  const AboutPage({super.key, this.showAppBar = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          color: AppColors.background,
          icon: Icon(Icons.arrow_back, size: 30),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Sobre',
          style: AppTextStyles.displaySmall.copyWith(color: AppColors.background),
        ),
        centerTitle: true,
        backgroundColor: AppColors.darkSecondary,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 16),

            CircleAvatar(
              radius: 50,
              backgroundImage: AssetImage('assets/images/logos/logo_estacionaai.png'),
            ),

            const SizedBox(height: 12),
            Text(
              "Estaciona Aí",
              style: AppTextStyles.headlineMedium.copyWith(
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "Encontre vagas de estacionamento facilmente onde quer que você esteja.",
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.black,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            Divider(color: Colors.black, thickness: 1),
            const SizedBox(height: 16),
            Text(
              "Versão 1.0.0",
              style: AppTextStyles.bodyLarge.copyWith(color: AppColors.black),
            ),
            const SizedBox(height: 12),
            Divider(color: Colors.black, thickness: 1),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () {
                  showLicensePage(
                    context: context,
                    applicationName: "Estaciona Aí",
                    applicationVersion: "1.0.0",
                    applicationLegalese: "© 2026 Equipe Estaciona Aí",
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: AppTextStyles.bodySmall,
                ),
                child: Text("Licenças de código aberto"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

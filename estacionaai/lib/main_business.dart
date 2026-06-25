import 'package:estacionaai/main_common.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/flavor_config.dart';
import 'core/constants/colors/app_colors.dart';

void main() {
  final businessConfig = FlavorConfig(
    appTitle: "Estac Aí Business",
    apiEndpoint: {
      Endpoints.items: "",
      Endpoints.details: "",
    },
    imageLocation: "assets/images/logos/logo_estacionaai_business.png",
    theme: ThemeData.dark().copyWith(
      primaryColor: AppColors.primaryDark,
    ),
    flavor: AppFlavor.business,
  );

  mainCommon(businessConfig);
}
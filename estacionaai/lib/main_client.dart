import 'package:estacionaai/main_common.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/flavor_config.dart';

import 'core/constants/colors/app_colors.dart';

void main() {
  final clientConfig = FlavorConfig(
    appTitle: "Estaciona Aí",
    apiEndpoint: {
      Endpoints.items: "",
      Endpoints.details: "",
    },
    imageLocation: "assets/images/logos/logo_estacionaai.png",
    theme: ThemeData.dark().copyWith(
      primaryColor: AppColors.primaryDark,
    ),
    flavor: AppFlavor.client,
  );

  mainCommon(clientConfig);
}